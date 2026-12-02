# Atomic multi-input recipe infrastructure — 2026-12-02

Stage 3, baseline `db62b5c`. Existing Jobs and the Farm bench now pay and refund
through one shared resource contract instead of each keeping its own payment code.
No recipe, price, number, screen, saved key or pacing value changed, and no gameplay
content was added. This is infrastructure only; Stage 4 features are untouched.

## What exists

- `contracts/resource_lane.gd`: a narrow port over one stock (held, room, take,
  give, and whether Reforge keeps it). Callbacks must return exact ints and an exact
  bool `true`; anything else counts as a refusal.
- `contracts/resource_ledger.gd`: the only payment engine. It owns no stock, recipe,
  price or clock. `can_pay`, `pay`, `can_refund` and `refund` work on the lanes it
  is given, and refuse without changing anything.
- `World` is the one composition point. It builds the lanes from the existing owners
  (Mining ore and bars through Forge, Automata Cogs, the Wallet, Farm crops and
  stocked items) and hands the ledger to Farm and Jobs. Components do not reach each
  other through Session.
- The Farm bench and Jobs accept a recipe list as well as the old cost dictionary.
  Shipped recipes still use the dictionary, so their old path and bytes are
  unchanged. `Forge` stays the only action that turns ore into bars.

## Resource ids

`ore` (the deepest tier at pay time), `ore:N` (one specific tier), `barN` (Forge
item N, bars and alloys), `cogs`, `crop:ID`, `item:ID`, and any other bare name for
a venture wallet currency. Repeated and aliased ids are added up before anything is
checked, so duplicate inputs cannot be paid twice or overflow while being counted.

## Safeguards

- **Atomic payment.** Normalize, then check every line against held stock, then take.
  A failed take rolls the earlier takes back; a failed rollback reports an error
  instead of pretending. The ledger sends no events; callers notify after the commit.
- **Large amounts.** Totals are built subtraction-first against the 2^63-1 ceiling,
  so a sum can never wrap. A wallet at its ceiling refuses a refund it cannot hold.
- **Receipts.** The Farm queue entry carries an optional `paid` receipt: resolved
  ids, amounts, queue identity, the Reforge epoch and each input's retention.
  Refunds read the receipt, never current prices or ore depth.
- **Reforge.** Ore and bars reset; the wallet, Cogs, crops and items are kept. After
  a Reforge, cancelling returns only the kept inputs, once. Inputs that a Reforge
  already reset never return, so a Reforge cannot be used to duplicate them.
- **Refund blocked.** If the room is not there or a provider is missing, nothing is
  changed and the receipt stays, so the player can cancel again later. A settled
  receipt refuses a second refund.
- **Missing providers.** A lane that is not bound disables the recipe instead of
  being treated as zero cost.
- **Legacy.** A queue entry with no `paid` key refunds exactly as before, at the same
  price. Jobs have no cancel, so they get atomic payment only.
- **Save.** `paid` is optional. `restore` keeps a receipt only if it is well formed
  and its epoch equals the entry's cycle; otherwise the entry loads without one.
  Amounts are saved as canonical decimal strings.
  Saved version stays 7, envelope 1, content 15; no top-level saved key changes,
  and `paid` is the only new field (optional, inside a Farm queue entry).

## Known trade-offs

- A queue entry with `inputs` whose receipt is missing or damaged cannot be cancelled:
  the cancel is refused and the work finishes. Returning kept inputs would need
  guessing from current prices, which can duplicate or lose resources, and dropping
  the entry would lose them. Entries without `inputs` are unaffected.
- A tampered save can inflate a receipt's amounts. This is not defended; a save file
  can already be edited to give anything. A receipt is trusted only after the
  shape, epoch and per-line limits check out.
- Stocked-item room is `20 - held - already queued of that id`, so a queued job that
  would overfill the lane blocks a refund until there is room.

## Review

An independent read-only review of the save/refund paths found no blockers and
accepted the three trade-offs above. It also noted tampering can set `keep` on ore or
bar lines. Its non-blocking concerns, kept as limits for later recipes:

- The wallet lane's give now succeeds only if the balance actually rose, so a missing
  wallet cannot mark a refund settled (fixed after the review).
- Bare ids outside the known currencies can be paid but have no refund room.
- A crop held above its limit has no room, so its receipt cannot be refunded until
  it drops (the legacy path clamped the excess silently).
- A recipe whose inputs include its own output item counts the entry being cancelled
  in the item room, understating it by one.
- Before a shipped item moves from `cost` to `inputs`, saves queued under the old
  form have no receipt and need a rule. Cancel is now refused without a receipt
  (adopted after the review), so such work finishes rather than being dropped.
- An older build loading a new save drops `paid` from queue entries.
- The cancel warning for an `inputs` recipe now says only the crops come back when
  there is no receipt; with a receipt it still reads the legacy view and can
  misdescribe the exact inputs.

## Checks

`tests/resource_ledger.gd` tests the contract alone with fake lanes.
`tests/resource_recipes.gd` runs it through real sessions: a seven-input mix of ore
tiers, bars, wallet shards, Cogs, crops and stocked items; short inputs per lane;
duplicate and aliased ids; the largest amounts and an overflow round trip; missing
Cogs, Farm and null-session providers; cancel; `Game.act`; save/reload mid-queue;
time away, short and long; cancel after Reforge; no room; six damaged receipts;
legacy entries; and Jobs through an Array cost. Mutating the epoch rule made both
suites fail. `component_architecture` now covers the two new modules and the
no-peer-through-Session rule.

Seed-77 two-cycle level-30 handoff pacing stays at 15.2 and 7.0 minutes, and the
historical equivalence traces are unchanged. Exact results are in the
[check evidence](evidence/resource-recipes-checks-2026-12-02.json).

All execution used temporary HOME/XDG profiles; no player saves. No UI changed, so
no new capture. No human playtest, multi-day simulation or device check. No push,
PR or merge. Stage 4 is not started.
