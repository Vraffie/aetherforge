# Farm extraction — 2026-12-02

Stage 2 component twelve, baseline `3fb310c`. Farm now privately owns plots,
crop/provision stocks, its serial paid bench, active meal/tonic slots, away-meal
preference, permanent pie ore, seeded draw counters, gleaming-floor selection and
fractional step carry. Transient away mode and derived effects remain unsaved.
All ten existing `ventures.farm` fields, types and tolerant merge/append/replacement
restore semantics are unchanged, including above-cap earned stocks and pie bonuses.
No save version, cost, duration, cap, effect, recipe, screen or action ID changes.

`contracts/farm_context.gd` exposes live primitive access/rank/floor/epoch/tier/seed
facts, the existing JobCosts capability, ordered refund capabilities and provision
actions. World constructs Farm and its stateless legacy presentation adapter;
only World imports the constructor. The owner imports no Session or sibling rules.
Pure crop/item lookups and display text live in own content, which uses existing
Jobs content for shared time formatting. Rules never require UI.

Replant retains harvest → plant/payment order; a refused debit restores the exact
private plots/crops snapshot. Craft retains crop debit → material payment → saved
epoch/tier capture. A refused debit restores exact crop state, including any zero
entries; it does not use tolerant save restore as rollback. Cancel preflights
current-epoch material providers before mutation, then returns crops, returns
materials in recipe order to the saved ore tier, and removes the queue entry.
After Reforge, cancellation needs no material provider and returns crops only.
Missing epoch facts refuse cancellation. Accepted refund delivery is synchronous;
general resource transactions, new recipes and receipts remain Stage 3.

Flasks retain preview → held-item decrement → application order. Missing Forge,
Kegs or Jobs ties cannot consume stock, and a refusing application restores the
exact held map. The Forge action advances only its existing running batch, with
the original Statistics update before completion; it cannot start a batch or
create another route to bars. Job flasks use the existing public shorten/rest
operations. Supported payment adapters now reject missing providers safely.

Growth, one bench completion per tick, play/fight/combat clocks, haste exclusions,
away preference and all RNG streams/counters remain unchanged. Expiring each slot
still refreshes Session bonuses immediately before the next slot/clock. Using
food/pies still refreshes combined venture effects. The stateless adapter forwards
these two distinct signals; away-mode changes use the direct channel, while the
away-meal preference itself emits none, as before. Restore emits no signals.
Missing seed facts do not consume a random draw. Reforge keeps the entire section
without resetting timers or adding refunds; prestige/floor-limit code is untouched.

Public projections replace raw reads in Ventures, the shell and existing tests.
Fixture setup creates owners through World/serializers, without production state
setters. Existing zero stock entries are canonicalized as old save restore does;
layout-only fixtures that changed a tonic ID now honor that item's existing saved
duration limit. Normal action data is unchanged. Tests still exercise full queues,
ripe/growing plots, replacement/cancel confirmations, clocks and 48 px targets.
The architecture manifest covers twelve owners, rejects recognized Farm state
bypasses and production dependency cycles, and lists all support imports.
The live resource audit points at the moved use rules.

Six additional pre-change traces cover active effects/queues/flasks, absent and
malformed sections, grandfathered stocks/timers, away meals and differing refund
epochs. All forty-six historical whole-save traces and UI projection hashes match
through actions, production, reload, Reforge/cancel and time away. Standalone tests
cover refused operations/rollback, saved-tier refunds, post-Reforge crop-only
cancel, one completion per tick, immediate per-slot callbacks, both effect paths,
away behavior, seed continuation and missing actual Forge/Kegs/payment providers.
Seed-77 two-cycle level-30 handoff pacing is byte-identical: 15.2 and 7.0 minutes.
Independent actual-code review found no blockers and ran no suites.
Official Godot 4.4.1 (49a5bc7b6): import, all 70 suites and startup pass (72/72).
One check group was interrupted during its last suite; completed checkpoints
were retained and that remaining suite was rerun successfully.
Exact engine/check results and hashes are in the accompanying
[evidence](evidence/farm-component-checks-2026-12-02.json).

All runs use temporary HOME/XDG, never player saves. Cultivation and Provisions
captures at phone 1206×2622 (390 logical width) and desktop are outside the repo,
with fresh/progressed fixtures. Fresh below-gate views are rendered directly for
review; production navigation/gates remain unchanged. No physical-device test,
human pacing study or multi-day simulation. Software OpenGL reports its existing
V-Sync warning. No new chains, push, PR or merge. Next: Market, then Research.
Stage 2 remains incomplete; final prestige/floor-limit migration needs permission.
