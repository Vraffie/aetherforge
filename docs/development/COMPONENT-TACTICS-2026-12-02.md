# Tactics extraction — 2026-12-02

Stage 2 owner twenty-two, baseline `6dbbd53`. Tactics owns its cards, modules,
research, loadout/presets, drop counters, history, companion waves and raid seals.
World constructs and binds it; the legacy path is a stateless adapter. Own
content holds unchanged static helpers and presentation/save constants. The
owner imports only content, Chance, Saved, unlock balance and TacticsContext.

Live primitive queries preserve observation timing. Target/preset state changes
before the live action; raid start observes the unspent seal and current kit,
then spends only on success. Research appends after successful Marks debit.
Wave readiness guarantees synchronous reward/statistics delivery; missing
providers disable that tie before mutation. Seal accrual, guaranteed seeded draws,
card/module ordering, spare payouts, live capped raid reward and notes retain
original order. No payout, price, formula, gate, screen or gameplay feature changes.

Saved keys/types and restore order are unchanged, including merge/append behavior,
readable oversized presets and grandfathered card levels. Public collection
queries are detached. Test fixture edits restore a fresh owner and rebind the
stable adapter through World; no production debug setter is introduced. Reforge
keeps the same data. No prestige or mine floor-limit authority moves here.

Six actual pre-change cases cover active, missing, malformed, grandfathered,
raid-spare and bad-history data. All 115 historical whole-save/action/view traces
match, including reload, Reforge and away. Standalone tests use public ports with
missing/refusing providers and inspect callback order, copied views, overflow
counters and tolerant restoration. Initial checks caught one remaining local
Bastion alias and one test-fixture assignment; both were corrected before final
checks. Independent actual-code review approved; reviewer ran no suites.

All 82 required checks (import, 80 suites, startup) passed on official Godot 4.4.1.
Seed-77 level-30 handoff pacing is byte-identical: 15.2 and 7.0 simulated minutes.
[Exact checks and hashes](evidence/tactics-component-checks-2026-12-02.json).
Fresh/progressed phone 1206×2622 (390 logical width) and desktop captures were
inspected outside the repository. Fresh projection was forced below the normal
gate for inspection; normal navigation is unchanged. All runs used temporary
HOME/XDG and synthetic saves. No physical-device test, human pacing study or
multi-day simulation. Software OpenGL emits its existing V-Sync warning.
No push, PR or merge. Stage 2 remains incomplete; persistence and the deferred
Mining/Guardians/prestige boundary remain. No new chains were started.
