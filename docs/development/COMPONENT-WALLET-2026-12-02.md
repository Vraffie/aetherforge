# Venture Wallet extraction — 2026-12-02

Stage 2 component seven, baseline `6475f49`. `components/wallet/component.gd` now
owns the five existing venture currency balances; `content/wallet.gd` contains
their unchanged IDs and saturation ceiling. No currency, screen, price or source
is added. The existing `ventures.wallet` saved map stays in precisely that place,
with canonical string values. World constructs the Wallet and injects its public
interface into the legacy Ventures adapter, whose held/give/spend methods delegate
to it. Jobs no longer debit the live balance dictionary. Existing upgrade/job
payment points remain unchanged and Game.act remains the player action boundary.

The owner has no Session or sibling imports and no independent production clock.
Public views/encode return detached maps; restore owns the original known-key
filter. All balances remain kept through Reforge. A legacy consumer without a
provider sees zero funds, cannot spend and safely disables the income tie. The
standalone owner needs no neighbors. Generic multi-input transactions/receipts
are not implemented here; those remain Stage 3.

The code is the truth for two legacy details: give/encode can retain zero entries,
but restore accepts only positive canonical strings for known IDs; missing or
malformed wallet sections replace balances with an empty map when Ventures is
being restored. These existing semantics are preserved rather than silently
normalizing or merging fields. Valid production grants retain original integer
saturation/arithmetic. Negative or insufficient calls to the new spend boundary
are rejected; all existing content costs are nonnegative.

Focused standalone, architecture, historical save/action, save-file, Ventures,
actions and resource-map checks passed on official Godot 4.4.1 (49a5bc7b6).
Four new pre-change traces (paid jobs/rewards, missing, malformed, unknown/zero
entries) match through spending, collection, Reforge and time away; twenty-four
historical whole-save traces now match in total. Seed-77 two-cycle level-30 handoff
pacing is byte-identical (15.2 and 7.0 minutes). Independent actual-code review
found no blockers; reviewer did not run suites. Full workflow passed:
import + 65 suites + startup = 67/67.
[Check evidence](evidence/wallet-component-checks-2026-12-02.json).

All execution used temporary HOME/XDG; no player saves. No UI source/layout/style
changed in this move, so no new visual capture was performed. No human pacing
playtest, multi-day simulation or physical-device verification. No push, PR or
merge. Next: Finds, then Ranks and Goals individually. Final prestige/floor-limit
migration still needs permission; Stage 3 and new chains remain deferred.
