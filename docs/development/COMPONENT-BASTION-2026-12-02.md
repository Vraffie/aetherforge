# Bastion extraction — 2026-12-02

Stage 2 component twenty-one, baseline `2128645`. Bastion exposes one public owner
while mutable combat/permanent state and run validation stay in private package
helpers. World alone constructs the owner. Own content holds the unchanged tables,
static math and schema constants. Domain Prototype and RunCodec paths become
stateless metadata/dispatch facades. The private Model's combat methods are
unchanged; moved math/tables and validator code were independently compared.

Public numeric/copied state queries and original actions replace production fields.
Explicit Marks debit/credit, raid run/summary credit, effect/loadout configuration,
pending-bar collection and bar-funded power actions replace outside writes.
Session preserves world/combat/provision clocks, wave events and statistics order;
Tactics still runs at the same point through public methods. The owner imports no
Session or sibling implementation. Its only external balance import is the existing
Mine power cost/cap; the public power action uses the existing stock payment port.
No new currency spending rule, payout, multiplier, cap, curve or price is added.

Wallet, permanent defense and runtime save sections keep their keys, types and
restore points. Existing run schema/rule identifiers, canonical counters, pause on
restore, damage/unsupported recovery and partial readable-count retention remain
unchanged. Old/grandfathered workshop and record acceptance is preserved. Reforge's
sole edit reads a detached first-wave record for its existing gate. It never resets
Bastion. Milestone bar payouts remain unchanged for the separate queued bridge task.
No mine floor-limit or prestige rules move.

Existing unit suites include hand-placed combat edge scenarios that the production
save validator should reject. They now use a test-only fixture/phase harness inside
the Bastion package. It returns no private model or live mutable collection; root
tests use its fixture API through tests/component_fixture. Architecture checks reject
production harness imports and sibling imports of private Model/RunCodec. Public
standalone tests exercise real owner methods, copied queries, resource payments,
wallet validation, deterministic resumed combat and retirement without the harness.
The old shot-input alias assertion now reads the copied public enemy view. Mutating
an enemy copy no longer silently edits the simulation; fixtures use the harness.

Eight actual pre-change traces cover active/paused/finished/missing/unsupported/
damaged runtime and grandfathered/invalid permanent defense. All 109 historical
whole-save traces match through combat, reload, Reforge and away. Initial import
checks caught mechanical annotation/constant/pacing setup migrations. Focused runs
caught remaining loop aliases and a detached pop fixture. Those were corrected.
The first pacing run caught a reflective status read; it now uses the public query,
with final checks rerun. Pacing scenario setup uses public wallet/defense restoration.
Seed-77 level-30 handoff pacing is byte-identical: 15.2 and 7.0 simulated minutes.
All 81 final required checks (import, 79 suites, startup) passed on official Godot 4.4.1.
Independent actual-code review approved; reviewer ran no suites.
[Exact final checks and hashes](evidence/bastion-component-checks-2026-12-02.json).

All runs use temporary HOME/XDG and synthetic saves. Fresh/progressed Bastion phone
1206×2622 (390 logical width) and desktop captures remain outside the repository.
No physical-device test, human pacing study or multi-day simulation. Software
OpenGL reports its existing V-Sync warning. No push, PR or merge. Next: Tactics,
then aggregate persistence. Mining and Guardians stay pending because their ceiling
and floor-limit authority overlap the reserved final checkpoint. Stage 2 remains
incomplete; prestige/floor-limit ownership requires owner permission. No new chains.
