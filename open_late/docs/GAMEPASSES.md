# Game Passes

## What ships in the repository

`src/ReplicatedStorage/Shared/Config.lua`:

| id | name | suggested price | perks |
| --- | --- | --- | --- |
| `vip` | Night Shift VIP | 249 R$ | VIP uniform, gold name tag, entrance animation, emotes, dressing room, decorations, profile frame, chat tag |
| `executive` | Midnight Executive | 399 R$ | Executive uniform, accessories, office decorations, victory animation, title, photo poses |
| `lucky` | Lucky Employee | 149 R$ | Lucky uniform, badge, emotes, profile decoration, checkout effects |

**Every `passId` is `0`.** Zero means "not configured": the shop shows the pass
as `NOT CREATED`, the prompt is never opened, and no cosmetic is ever granted.
That is the whole point — this repository cannot know your product ids, and it
will not invent them.

## Creating the passes (Creator Dashboard, manual)

1. Open <https://create.roblox.com/dashboard/creations>.
2. Pick this experience — it must be the **personal** experience, not a group
   one, matching `EXPERIENCE_OWNERSHIP = "PERSONAL"`.
3. Left rail → **Monetization → Passes → Create a Pass**.
4. For each of the three:
   * Name: `Night Shift VIP`, `Midnight Executive`, `Lucky Employee`.
   * Description: copy the `blurb`/`perks` from `Config.Passes`.
   * Icon: 512×512 PNG (not included here — supply your own art).
   * Price: 249 / 399 / 149 R$ (or your own; the shop reads the live price).
   * Save, then open the pass and copy the **asset id** (the number in the URL).
5. Paste each id into `Config.Passes`:

```lua
{ id = "vip",       passId = 1234567890, ... },
{ id = "executive", passId = 1234567891, ... },
{ id = "lucky",     passId = 1234567892, ... },
```

6. Rebuild (`./tools/check.sh` rebuilds and re-verifies) and republish.
7. Buy one with a test account and confirm the grant appears in the audit log as
   `pass.granted`.

## How a grant actually happens

```
PromptGamePassPurchaseFinished(player, passId, wasPurchased)
  → pass = Config.PassByProductId(passId)      -- unconfigured ids never match
  → if not wasPurchased: answer "cancelled", stop
  → GamePassService.Owns(player, pass)         -- MarketplaceService:UserOwnsGamePassAsync
        three attempts; any failure = not owned
  → only if true: profile.passes[pass.id] = true, cosmetics applied, profile saved
  → PurchaseResult("granted") + HudUpdate
```

Consequences worth knowing:

* The purchase event is treated as a **hint**, never as proof.
* A cancelled purchase, a failed verification, or an unconfigured pass grants
  nothing and is audited (`pass.cancelled`, `pass.unverified`, `pass.prompt`
  denied).
* Ownership is re-checked on join (`GamePassService.Refresh`), so a refund or a
  pass removed from the experience removes the cosmetic on the next session.
* The shop shows the **live Roblox price** (`GetProductInfo`) when a pass is
  configured, and the suggested price is never shown as if it were real.

## Perks: what is cosmetic today

Uniforms and tags are represented as `profile.cosmetics` (`tag`, `frame`,
`title`, `uniform`) and shown in the HUD's profile card. The dressing-room and
office decorations from the brief are **not built yet** — they are listed in
`docs/EXPANSION.md` as the next cosmetic step, together with the actual
character-uniform swap (which needs the classic clothing asset ids the owner
must upload).

No perk grants gameplay advantage: no extra cash, no faster till, no bigger
inventory. That is deliberate — paid advantages in a co-op shift make the shop
unpleasant.
