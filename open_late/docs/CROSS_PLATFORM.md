# Cross-platform, input and interface system

## What "cross-platform" means in this codebase

One interface, three input modes, no device-specific forks of the game logic.
Every platform plays the same store, the same shift and the same admin panel.

| platform | input mode | how it is handled |
| --- | --- | --- |
| Windows / macOS | `keyboard` | mouse UI, keyboard shortcuts, hover states, ProximityPrompt with `E` |
| Android / iOS phones | `touch` | tap UI, native touch joystick/camera, tappable prompts (`ClickablePrompt = true`), 48 px targets, compact HUD |
| Android / iPad tablets | `touch` | tablet layout: wider panel, two-column content, larger margins |
| Xbox / PlayStation | `gamepad` | `GuiService` navigation with a custom selection ring, face-button prompts, D-pad shortcuts, `B` to go back |

Progression is server-side (`OpenLate_Players_v1`), so the same account continues
on any device: cash, level, reputation, passes, upgrades, settings, mission
progress and story discoveries all live on the profile, not on the client.

## Input abstraction — `ReplicatedStorage/Modules/InputMap.lua`

Nothing in the gameplay code names a key. It asks for an action:

```lua
InputMap.OnAction("interact", fn)      -- E / X / a tapped prompt
InputMap.Hint("interact")              --> "E" | "X" | "USE"
InputMap.Describe("interact", "work")  --> "E to work" | "tap USE to work"
```

Bindings (change them in one table):

| action | keyboard | gamepad | touch |
| --- | --- | --- | --- |
| interact | E | X | prompt tap / USE |
| sprint | Left Shift | L3 | RUN |
| inventory | Tab | Y | BAG |
| jobs | J | D-pad up | JOBS |
| shop | B | D-pad right | SHOP |
| journal | N | D-pad left | LOG |
| emotes | M | D-pad down | EMOTE |
| missions | K | RB | MISSIONS |
| settings | P | Start | MENU |
| admin | F2 | View/Select | ADMIN |
| back | Escape | B | BACK |

`UserInputService.LastInputTypeChanged` switches the mode live: pick up a
controller mid-shift and every label in the HUD, the hint bar and the panel
relabels itself. The mode also decides layout (`UiKit.Metrics()`).

## Responsive system — `ReplicatedStorage/Modules/UiKit.lua`

`UiKit.Metrics()` is recomputed from the real viewport and the real input mode:

```lua
{ compact, regular, wide, portrait, touch, gamepad, keyboard,
  targetSize, margin, columns, width, height }
```

* **compact** (phone, or a narrow window): one column, stacked cards, the
  Control Center rail becomes a horizontal strip, the hint bar hides, targets grow.
* **regular** (laptop, tablet landscape): side rail, two columns.
* **wide** (≥1400 px): wider rail, three-column stat grids, larger banners.

Sizing rules the widgets follow: scale-based `UDim2` for layout, offset only for
internal spacing, `AnchorPoint` on anything floating, `UIListLayout` /
`UIGridLayout` for flow, `UIPadding` for breathing room, `UITextSizeConstraint`
on scaled text, `AutomaticCanvasSize` on scrolling panels, `ScreenInsets =
DeviceSafeInsets` + `ClipToDeviceSafeArea` on every `ScreenGui` so notches, punch
holes and TV overscan never eat a button.

Type scale is shared: `Small 12/13, Body 14/15, Title 18/19` (touch bumps each by
one step). Fonts: `Gotham` display, `GothamMedium` labels, `Code` for money,
clock and audit numbers.

## Console

* `GuiService.AutoSelectGuiEnabled = true` and `GuiNavigationEnabled` when a
  gamepad is in use.
* Every interactive element is `Selectable` with a `SelectionOrder`;
  panel containers are `SelectionGroup`s so focus cannot wander behind a modal.
* `ScreenGui.SelectionImageObject` is a rounded cyan ring (`UiKit.SelectionImage`)
  so the selected button is always visible.
* `UiKit.ChainFocus(buttons, "horizontal"|"vertical")` wires explicit
  `NextSelection*` links where Roblox's default order would jump.
* `B` closes a modal or the Control Center (`InputMap.OnAction("back")`).

## Comfort and accessibility

Settings (server-stored, per player, clamped server-side):

| setting | effect |
| --- | --- |
| music / sfx / ambience | three independent volume groups for the audio cues |
| camera sensitivity | applied to `MouseDeltaSensitivity` and `GamepadCameraSensitivity` |
| interface scale | `UiKit.UiScale`, clamped 0.8–1.25 |
| reduced motion | `UiKit.ReducedMotion` → every tween becomes instant; camera pans and prop idles stop |
| screen shake | read by anything that shakes; off means no shake |

Text is never below 11 px at 1080p, buttons are ≥38 px (≥48 px on touch), and no
action requires rapid input: station work has a cooldown, not a timing window.

## Device emulator matrix (to run in Studio — not yet run)

Studio → **Test → Device** for each of:

| device | orientation | what to check |
| --- | --- | --- |
| iPhone SE / small Android | portrait + landscape | HUD does not cover the character, prompt tappable, hint bar hidden |
| iPhone 15 / large Android | portrait + landscape | panel fills the screen, no clipped text |
| iPad / Android tablet | landscape | two-column Control Center, rail visible |
| 1366×768 laptop | landscape | default layout, rail + content |
| 1920×1080 | landscape | wide layout, three-column stats |
| 2560×1080 ultrawide | landscape | no stretched panels, banner stays centred |
| any Xbox/PS layout | — | D-pad reaches every button, B backs out, selection ring visible |

Screens to open on each: title card, shift report, main HUD, job picker, shop (**The After Hours
Collection**), journal, missions, settings, Control Center (dashboard, players,
staff, logs, console), a confirm dialog, and a Game Pass purchase prompt.

## What has and has not been verified

Verified here: the layout code compiles, the input map is declared once and used
everywhere, the server clamps comfort settings (60 tests), the place builds with
all 34 animated props and 22 touch-capable prompts.

**Not verified:** none of this has been rendered on a real device or in Studio.
Emulator and real-device passes are the next step, and `docs/TESTING.md` lists
them as outstanding rather than done.
