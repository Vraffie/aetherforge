# Mining extraction — 2026-12-02

Stage 2 owner twenty-four, baseline `8f61d0b`. Mining owns Grid state plus pickaxe/
tool levels, critical counts, automatic mining and refill timers previously held
by Session. Its content owns unchanged curve/upgrade/swing helpers; legacy paths
remain metadata facades. World constructs the owner and live primitive context.
No sibling implementation or Session enters Mining. Public queries are detached.

Existing formulas, integer rounding, seeded crit/Farm draws, overflow/tiny-hit
refusal and per-hit reward order remain unchanged. World applies chest, geode,
Lode, Vein, XP, statistics and venture events synchronously after each accepted
hit. A standalone two-hit test changes ore percent from the first notification
and proves the second hit sees it. Refill, automaton work and automatic pick
retain their phase order and haste behavior. The idle Guardian adapter avoids
building damage facts only when both fight/cooldown are zero, when no state changes.

Upgrade payment uses existing Forge stock actions; ore rows aggregate/preflight
before debit using the previous Forge atomic validation. This is not Stage 3
multi-input crafting. Missing producers suspend hit/purchase ties before mutation;
actual-composition tests disconnect XP, Bastion, Kegs and Forge and verify exact
Mining and bar-stock retention. Independent review caught an incomplete callback
preflight; the final fix covers all effect-rebuild producers. Review approved;
reviewer ran no suites.

Flat keys/types/version remain unchanged. Header, ores, levels/crit, auto and
progress restore fragments stay at their original aggregate phases. Legacy single
ore, removed feeder refund, grandfathered levels and timer clamps are retained.
Reforge preserves owner identity while resetting Grid, then damage/timers/ordinary
levels at the original points. Critical counts, auto entitlement/on and Workshop
levels remain kept. Pay stays level-based. No prices, caps, limits, rewards, gates,
ore distribution, screens or production routes change. Existing bar jobs remain
crate 8, foundry 60 and survey 12 with their original scaling.

Ten actual pre-change cases cover ready/cleared/last-floor, full ore, grandfathered
levels, malformed node/ore, legacy single ore/feeder and missing crit data. All
133 historical whole-save/action traces match through strikes, upgrades, reload,
Reforge and away. Initial checks found a few old fixture aliases and one saved
Dictionary incorrectly treated as a provider; those fixtures were corrected.
Public standalone tests also cover missing providers, copied state, ordered reset,
ore saturation and atomic duplicate/overflow costs. Synthetic raw edge setups
stay inside a package-owned test-only harness, forbidden to production imports.

All 84 required checks (import, 82 suites, startup) passed on official Godot 4.4.1.
Seed-77 level-30 handoff pacing is byte-identical: 15.2 and 7.0 simulated minutes.
[Exact final checks and hashes](evidence/mining-component-checks-2026-12-02.json).
Fresh/progressed Mine and Forge captures at phone 1206×2622 (390 logical width) and
desktop were inspected outside the repository. No visual design change. Fresh
Forge was rendered through fixture navigation for review. All runs used temporary
HOME/XDG and synthetic saves. No real saves, physical-device test, human pacing
study or multi-day run. Software OpenGL emits its existing V-Sync warning.

No push, PR or merge. Next: Prestige/Bench/Heirlooms, then aggregate persistence,
clock/away ownership and final architecture audit. Stage 2 remains incomplete;
no new supply chains or bridge features were started.

Follow-up correction: Bench's full check found that the final unused-import
cleanup removed Session.Upgrades after Mining's balance suite had run. The next
Bench commit restores that calibration metadata alias and repeats its affected
check group. The Mining trace/pacing evidence remains valid; the cleaned Mining
commit alone had that balance-suite parse failure, not a gameplay-rule change.
