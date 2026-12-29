# GAME PASS CONFIGURATION — THE AFTER HOURS COLLECTION

## Current state, stated plainly

```
Config.Passes = {
  { id = "vip",       passId = 0, name = "Night Shift VIP",     suggestedPrice = 249 },
  { id = "executive", passId = 0, name = "Midnight Executive",  suggestedPrice = 399 },
  { id = "lucky",     passId = 0, name = "Lucky Employee",      suggestedPrice = 149 },
}
```

**`passId = 0` means "not published".** In that state the shop shows the card as
*not published*, the purchase button does nothing, and `GamePassService` grants
nothing. No test, document or UI in this project claims these passes exist.

## What is already implemented

* `MarketplaceService:UserOwnsGamePassAsync` check on the **server**, re-run on
  join and after a purchase prompt returns, retried up to three times — a failed
  check is treated as *not owned*, never as *owned*;
* `ProcessReceipt`-independent pass flow: the client asks for a prompt, the server
  builds it, and ownership is re-read from MarketplaceService afterwards — a
  client message never grants a pass;
* cancelled and failed purchases handled: `PurchaseResult` reports
  `"cancelled"` / `"unverified"` (ownership could not be confirmed) and nothing is
  granted; only `"granted"` follows a positive server check;
* `owned` state pushed to the client (`ShopData`), shown as an amber OWNED chip;
* cosmetic rewards applied from the verified pass only (`cosmetics` on the
  profile: uniform, tag, frame, title);
* unconfigured ids are refused by `Config.IsConfigured(pass)` before any
  MarketplaceService call is made.

## Publish procedure (Owner, Creator Dashboard — cannot be done here)

For each of the three passes:

1. Creator Dashboard → the **personal** experience owned by `2486653722` →
   **Monetization → Passes → Create a Pass**.
2. Name it exactly:
   * Night Shift VIP — 249 R$
   * Midnight Executive — 399 R$
   * Lucky Employee — 149 R$
3. Upload an icon (512×512). The palette and the collection header in the shop
   expect: VIP amber, Executive cyan, Lucky purple.
4. Set the price to the suggested value; enabling regional pricing is fine.
5. Copy the **asset id** of each pass (not the experience id).
6. Paste into `Config.Passes[i].passId`.
7. Run `python3 tools/build_place.py` and re-run `./tools/check.sh`. The
   "no invented ids" test intentionally fails once a real id exists — update that
   assertion in the same commit, quoting the id, because that is the evidence
   that it is real.
8. Buy each pass in a test server and confirm OWNED appears **and** the cosmetic
   is applied server-side before claiming it works.

## Reward previews (cosmetic only)

| pass | reward | where it shows |
| --- | --- | --- |
| Night Shift VIP | uniform + gold name tag + entrance emote | profile, HUD name line, emotes panel |
| Midnight Executive | profile frame + title + checkout shimmer | profile, results card |
| Lucky Employee | lucky charm emote + cyan tag | emotes panel, HUD |

None of these alter cash, XP, reputation, station speed or mission progress.
There is no pay-to-win path in this configuration.

## Verification status

* Server-side verification, refusal of unconfigured ids, and "a client message
  cannot grant a pass" are covered by the mock-server tests.
* **Not verified against live MarketplaceService** — requires a published
  experience. Blocked on the Owner, not on the code.
